(* Upstream unit-test assertion-semantics pins for
   install-context (17 fns: lib_tests 15 incl. bundle_tests 2,
   one windows-only), diagnostics (2) and http-headers-helper
   (1): 20 cases, a separate series beside the 640-case
   registry and the earlier unit series, same convention.
   The bodies live in this partition
   (Codex_config_feature_configs install-context,
   Codex_config_diagnostics_gauges,
   Codex_config_headers_helper_keyring).  Input ->
   output/state/error semantics only; no upstream test code
   is transcribed.

   Lion four-class split of the 20:
   - pure semantic (A): package-manager override precedence,
     brew prefixes, host fallback naming, gauge guard
     lifetime/registration, headers credential non-exposure;
   - mock IO (B): real temp-package filesystem through the
     production layout/method/rg/bundled-resource/host/stamp
     decisions (canonicalize, is_dir/is_file, metadata read
     and stamp are the real filesystem), real /proc statm
     resident-memory shape;
   - blocked (C): sub-arms only -- the WinGet arm's real
     Windows host observation (the metadata gate itself runs
     here through the windows facts flag over a real package
     dir), macOS/Windows process-memory syscalls;
   - implementation detail (D): executable stamp modelled
     as (size, mtime) pair identity, gauge identity by
     declaration id.

   Negative probes ride inside the checks, fail-open first:
   a resource/host/rg directory never satisfies a file
   lookup, symlinked host files do, standalone detection
   requires the releases root (a sibling prefix does not
   count), brew requires macOS and a component prefix,
   package manifest decode rejects duplicate version
   fields, trailing garbage, nested-first version keys,
   non-string/missing version and invalid semver
   prerelease shapes while duplicate unknown fields and
   build metadata stay accepted, WinGet layout requires
   layoutVersion exactly 1 naming the exact executable,
   decrement never registers a gauge and saturates at
   zero, and every invalid headers output (duplicate exact
   and case-variant names, CRLF injection, non-string
   value, bad name, non-object) fails without the
   credential appearing in the error or the Debug shape. *)

module F = Codex_config.Codex_config_feature_configs
module G = Codex_config.Codex_config_diagnostics_gauges
module H = Codex_config.Codex_config_headers_helper_keyring

let results : (string, bool) Hashtbl.t = Hashtbl.create 32

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

(* ---------- real filesystem facts ---------- *)

let counter = ref 0

let temp_dir () =
  incr counter;
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-ut8-config-%d-%d" (Unix.getpid ()) !counter)
  in
  Unix.mkdir base 0o755;
  base

let mkdirs path =
  let rec go p =
    if p = "/" || p = "." || Sys.file_exists p then ()
    else begin
      go (Filename.dirname p);
      Unix.mkdir p 0o755
    end
  in
  go path

let write_file path contents =
  mkdirs (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  try
    let ic = open_in_bin path in
    let buf = Buffer.create 256 in
    let chunk = Bytes.create 4096 in
    let rec go () =
      let n = input ic chunk 0 4096 in
      if n > 0 then begin
        Buffer.add_subbytes buf chunk 0 n;
        go ()
      end
    in
    go ();
    close_in ic;
    Some (Buffer.contents buf)
  with _ -> None

let facts ?(macos = false) ?(windows = false) () : F.install_facts21 =
  { F.if21_is_macos = macos;
    if21_is_windows = windows;
    if21_canonicalize =
      (fun p -> try Some (Unix.realpath p) with _ -> None);
    if21_is_dir =
      (fun p ->
        try (Unix.stat p).Unix.st_kind = Unix.S_DIR with _ -> false);
    if21_is_file =
      (fun p ->
        try (Unix.stat p).Unix.st_kind = Unix.S_REG with _ -> false);
    if21_read_file = read_file;
    if21_stamp =
      (fun p ->
        try
          let st = Unix.stat p in
          Some (Int64.of_int st.Unix.st_size, st.Unix.st_mtime)
        with _ -> None) }

let canon p = Unix.realpath p
let join = Filename.concat
let host_name = "codex-code-mode-host"
let metadata = "codex-package.json"

let package_with ~resources_host ~bin_host =
  let package = temp_dir () in
  let bin = join package "bin" in
  let resources = join package "codex-resources" in
  mkdirs bin;
  mkdirs resources;
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  if bin_host then write_file (join bin host_name) "legacy host";
  if resources_host then
    write_file (join resources host_name) "managed host";
  (package, bin, resources, exe)

(* ---------- install-context: code-mode host ---------- *)

let () =
  let _package, _bin, resources, exe =
    package_with ~resources_host:true ~bin_host:true
  in
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check
    "code_mode_host_program_prefers_package_resource_over_legacy_binary"
    (F.install21_code_mode_host_program (facts ()) ctx (Some exe)
     = join (canon resources) host_name)

let () =
  let _package, _bin, resources, exe =
    package_with ~resources_host:true ~bin_host:false
  in
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check
    "code_mode_host_program_uses_package_resource_without_legacy_binary"
    (F.install21_code_mode_host_program (facts ()) ctx (Some exe)
     = join (canon resources) host_name)

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  let resources = join package "codex-resources" in
  mkdirs bin;
  mkdirs (join resources host_name);
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  write_file (join bin host_name) "legacy host";
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check
    "code_mode_host_program_ignores_resource_directory_and_uses_legacy_binary"
    (F.install21_code_mode_host_program (facts ()) ctx (Some exe)
     = join (canon bin) host_name)

(* ---------- install-context: standalone ---------- *)

let () =
  let home = temp_dir () in
  let release =
    join home "packages/standalone/releases/1.2.3-x86_64-unknown-linux-musl"
  in
  let resources = join release "codex-resources" in
  mkdirs resources;
  let exe = join release "codex" in
  write_file exe "";
  write_file (join release host_name) "";
  write_file (join resources host_name) "managed host";
  write_file (join resources "rg") "";
  write_file (join resources "codex-test-helper") "";
  let modified = (Unix.stat exe).Unix.st_mtime in
  let ctx =
    F.install21_from_exe (facts ()) None (Some exe) None (Some home)
  in
  let method_ok =
    match ctx.F.ic21_method with
    | F.Method_standalone21
        { m21_release_dir; m21_resources_dir; m21_platform } ->
        m21_release_dir = canon release
        && m21_resources_dir = Some (canon resources)
        && m21_platform = F.Standalone_unix21
    | _ -> false
  in
  let stamp_ok = ctx.F.ic21_executable_stamp = Some (0L, modified) in
  let host_from_exe_ok =
    F.install21_code_mode_host_program (facts ()) ctx (Some exe)
    = join (canon resources) host_name
  in
  let bundled_ok =
    F.install21_bundled_resource (facts ()) ctx "codex-test-helper"
    = Some (join (canon resources) "codex-test-helper")
    && F.install21_rg_command (facts ()) ctx
       = join (canon resources) "rg"
  in
  let stamp_seq =
    let f = facts () in
    let first = F.install21_matches_stamp f ctx exe = Some true in
    Unix.utimes exe 0.0 0.0;
    let epoch = F.install21_matches_stamp f ctx exe = Some false in
    write_file exe "x";
    Unix.utimes exe modified modified;
    let resized = F.install21_matches_stamp f ctx exe = Some false in
    Unix.unlink exe;
    let gone = F.install21_matches_stamp f ctx exe = None in
    first && epoch && resized && gone
  in
  (* negative: sibling of the releases root is not standalone *)
  let outside =
    join home "packages/standalone/releases-other/1.2.3/codex"
  in
  write_file outside "";
  let outside_ctx =
    F.install21_from_exe (facts ()) None (Some outside) None (Some home)
  in
  check "detects_standalone_install_from_release_layout"
    (method_ok && ctx.F.ic21_package_layout = None && stamp_ok
     && host_from_exe_ok && bundled_ok && stamp_seq
     && outside_ctx.F.ic21_method = F.Method_other21)

let () =
  let home = temp_dir () in
  let release =
    join home "packages/standalone/releases/1.2.3-x86_64-unknown-linux-musl"
  in
  mkdirs release;
  let exe = join release "codex" in
  write_file exe "";
  let ctx =
    F.install21_from_exe (facts ()) None (Some exe) None (Some home)
  in
  check "standalone_rg_falls_back_when_resources_are_missing"
    (F.install21_rg_command (facts ()) ctx = "rg"
     && F.install21_rg_command (facts ~windows:true ()) ctx = "rg.exe")

(* ---------- install-context: package layout ---------- *)

let manifest_of contents =
  let package = temp_dir () in
  let bin = join package "bin" in
  mkdirs bin;
  write_file (join package metadata) contents;
  let exe = join bin "codex" in
  write_file exe "";
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  F.install21_package_manifest (facts ()) ctx

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  let resources = join package "codex-resources" in
  let path_dir = join package "codex-path" in
  mkdirs bin;
  mkdirs resources;
  mkdirs path_dir;
  write_file (join package metadata)
    "{\n  \"layoutVersion\": 1,\n  \"version\": \"1.2.3\",\n  \
     \"target\": \"x86_64-unknown-linux-musl\",\n  \"variant\": \
     \"codex\",\n  \"entrypoint\": \"bin/codex\",\n  \
     \"resourcesDir\": \"codex-resources\",\n  \"pathDir\": \
     \"codex-path\"\n}\n";
  let exe = join bin "codex" in
  write_file exe "";
  write_file (join bin host_name) "";
  write_file (join resources "codex-test-helper") "";
  write_file (join path_dir "rg") "";
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  let layout_ok =
    match ctx.F.ic21_package_layout with
    | Some l ->
        l.F.pl21_package_dir = canon package
        && l.F.pl21_bin_dir = canon bin
        && l.F.pl21_resources_dir = Some (canon resources)
        && l.F.pl21_path_dir = Some (canon path_dir)
    | None -> false
  in
  (* manifest decode negative probes (serde derive + semver) *)
  let manifest_probes =
    manifest_of "{\"version\":\"1.2.3\",\"version\":\"4.5.6\"}" = None
    && manifest_of "{\"version\":\"1.2.3\"} garbage" = None
    && manifest_of
         "{\"x\":{\"version\":\"9.9.9\"},\"version\":\"1.2.3\"}"
       = Some "1.2.3"
    && manifest_of "{\"version\":123}" = None
    && manifest_of "{}" = None
    && manifest_of "[]" = None
    && manifest_of "{\"version\":\"1.2.3-\"}" = None
    && manifest_of "{\"version\":\"1.2.3-alpha..1\"}" = None
    && manifest_of "{\"version\":\"1.2.3-01\"}" = None
    && manifest_of "{\"version\":\"01.2.3\"}" = None
    && manifest_of "{\"version\":\"1.2\"}" = None
    && manifest_of "{\"version\":\"1.2.3+build.01\"}"
       = Some "1.2.3+build.01"
    && manifest_of "{\"version\":\"1.2.3-alpha.1\"}"
       = Some "1.2.3-alpha.1"
    && manifest_of "{\"a\":1,\"a\":2,\"version\":\"1.2.3\"}"
       = Some "1.2.3"
    && manifest_of "{\"vers\\u0069on\":\"1.2.3\"}" = Some "1.2.3"
  in
  check "detects_package_layout_independently_from_install_method"
    (ctx.F.ic21_method = F.Method_other21 && layout_ok
     && F.install21_package_manifest (facts ()) ctx = Some "1.2.3"
     && F.install21_code_mode_host_program (facts ()) ctx (Some exe)
        = join (canon bin) host_name
     && F.install21_rg_command (facts ()) ctx
        = join (canon path_dir) "rg"
     && F.install21_bundled_resource (facts ()) ctx "codex-test-helper"
        = Some (join (canon resources) "codex-test-helper")
     && manifest_probes)

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  mkdirs bin;
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  let target = join package "host-target" in
  write_file exe "";
  write_file target "";
  Unix.symlink target (join bin host_name);
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check "code_mode_host_program_accepts_symlinks_to_files"
    (F.install21_code_mode_host_program (facts ()) ctx (Some exe)
     = join (canon bin) host_name)

let () =
  let home = temp_dir () in
  let package =
    join home "packages/standalone/releases/1.2.3-x86_64-unknown-linux-musl"
  in
  let bin = join package "bin" in
  let resources = join package "codex-resources" in
  let path_dir = join package "codex-path" in
  mkdirs bin;
  mkdirs resources;
  mkdirs path_dir;
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  write_file (join resources "codex-test-helper") "";
  write_file (join path_dir "rg") "";
  let ctx =
    F.install21_from_exe (facts ()) None (Some exe) None (Some home)
  in
  let method_ok =
    match ctx.F.ic21_method with
    | F.Method_standalone21 { m21_release_dir; m21_resources_dir; _ } ->
        m21_release_dir = canon package
        && m21_resources_dir = Some (canon resources)
    | _ -> false
  in
  let layout_ok =
    match ctx.F.ic21_package_layout with
    | Some l ->
        l.F.pl21_package_dir = canon package
        && l.F.pl21_bin_dir = canon bin
        && l.F.pl21_path_dir = Some (canon path_dir)
    | None -> false
  in
  check "standalone_package_layout_keeps_standalone_install_method"
    (method_ok && layout_ok
     && F.install21_rg_command (facts ()) ctx
        = join (canon path_dir) "rg"
     && F.install21_bundled_resource (facts ()) ctx "codex-test-helper"
        = Some (join (canon resources) "codex-test-helper"))

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  let path_dir = join package "codex-path" in
  mkdirs bin;
  mkdirs path_dir;
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  write_file (join path_dir "rg") "";
  let ctx =
    F.install21_from_exe (facts ()) None (Some exe)
      (Some F.Method_npm21) None
  in
  check "npm_managed_package_keeps_package_layout"
    (ctx.F.ic21_method = F.Method_npm21
     && ctx.F.ic21_package_layout <> None
     && F.install21_rg_command (facts ()) ctx
        = join (canon path_dir) "rg")

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  mkdirs bin;
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check "standalone_package_rg_falls_back_when_codex_path_is_missing"
    (F.install21_rg_command (facts ()) ctx = "rg")

let () =
  let package = temp_dir () in
  let bin = join package "bin" in
  let resources = join package "codex-resources" in
  let path_dir = join package "codex-path" in
  mkdirs bin;
  mkdirs (join bin host_name);
  mkdirs (join resources "codex-test-helper");
  mkdirs (join path_dir "rg");
  write_file (join package metadata) "{}";
  let exe = join bin "codex" in
  write_file exe "";
  let fallback_exe = join package "fallback-codex" in
  write_file fallback_exe "";
  let ctx = F.install21_from_exe (facts ()) None (Some exe) None None in
  check "bundled_file_lookups_ignore_directories"
    (F.install21_code_mode_host_program (facts ()) ctx
       (Some fallback_exe)
     = join package host_name
     && F.install21_rg_command (facts ()) ctx = "rg"
     && F.install21_bundled_resource (facts ()) ctx "codex-test-helper"
        = None)

let () =
  let ctx =
    { F.ic21_method = F.Method_other21;
      ic21_package_layout = None;
      ic21_executable_stamp = None }
  in
  check "code_mode_host_program_is_next_to_the_executable_even_when_missing"
    (F.install21_code_mode_host_program (facts ()) ctx
       (Some "/opt/codex/bin/codex")
     = "/opt/codex/bin/codex-code-mode-host")

let () =
  let ctx =
    { F.ic21_method = F.Method_other21;
      ic21_package_layout = None;
      ic21_executable_stamp = None }
  in
  check
    "code_mode_host_program_falls_back_to_its_name_when_executable_is_unknown"
    (F.install21_code_mode_host_program (facts ()) ctx None = host_name)

let () =
  let stamp = (facts ()).F.if21_stamp "/tmp/codex" in
  let probe method_ =
    let ctx =
      F.install21_from_exe (facts ()) None (Some "/tmp/codex")
        (Some method_) None
    in
    ctx.F.ic21_method = method_
    && ctx.F.ic21_package_layout = None
    && ctx.F.ic21_executable_stamp = stamp
  in
  (* env presence precedence: vite-plus > pnpm > npm > bun,
     empty value still counts as present upstream *)
  let env_ok =
    F.install21_env_override (fun _ -> true)
    = Some F.Method_vite_plus21
    && F.install21_env_override
         (fun n -> n <> "CODEX_MANAGED_BY_VITE_PLUS")
       = Some F.Method_pnpm21
    && F.install21_env_override
         (fun n ->
           n = "CODEX_MANAGED_BY_NPM" || n = "CODEX_MANAGED_BY_BUN")
       = Some F.Method_npm21
    && F.install21_env_override (fun n -> n = "CODEX_MANAGED_BY_BUN")
       = Some F.Method_bun21
    && F.install21_env_override (fun _ -> false) = None
  in
  check "package_manager_method_overrides_take_precedence"
    (probe F.Method_vite_plus21 && probe F.Method_pnpm21
     && probe F.Method_npm21 && probe F.Method_bun21 && env_ok)

let () =
  let ctx =
    F.install21_from_exe (facts ~macos:true ()) None
      (Some "/opt/homebrew/bin/codex") None None
  in
  let usr_local =
    F.install21_from_exe (facts ~macos:true ()) None
      (Some "/usr/local/bin/codex") None None
  in
  let not_macos =
    F.install21_from_exe (facts ()) None
      (Some "/opt/homebrew/bin/codex") None None
  in
  let sibling =
    F.install21_from_exe (facts ~macos:true ()) None
      (Some "/opt/homebrew-other/bin/codex") None None
  in
  check "brew_is_detected_on_macos_prefixes"
    (ctx.F.ic21_method = F.Method_brew21
     && ctx.F.ic21_package_layout = None
     && usr_local.F.ic21_method = F.Method_brew21
     && not_macos.F.ic21_method = F.Method_other21
     && sibling.F.ic21_method = F.Method_other21)

(* ---------- install-context: bundle + winget ---------- *)

let () =
  let home = temp_dir () in
  let package = join home "packages/standalone/releases/test" in
  let executable = join package "CodexCLI.app/Contents/MacOS/codex" in
  mkdirs (Filename.dirname executable);
  write_file executable "";
  List.iter
    (fun d -> mkdirs (join package d))
    [ "bin"; "codex-resources"; "codex-path" ];
  write_file (join package metadata) "{\"version\":\"1.2.3\"}";
  let ctx =
    F.install21_from_exe (facts ~macos:true ()) None (Some executable)
      None (Some home)
  in
  let canon_package = canon package in
  let method_ok =
    match ctx.F.ic21_method with
    | F.Method_standalone21 { m21_release_dir; m21_resources_dir; _ } ->
        m21_release_dir = canon_package
        && m21_resources_dir
           = Some (join canon_package "codex-resources")
    | _ -> false
  in
  let layout_ok =
    match ctx.F.ic21_package_layout with
    | Some l ->
        l.F.pl21_package_dir = canon_package
        && l.F.pl21_bin_dir = join canon_package "bin"
        && l.F.pl21_resources_dir
           = Some (join canon_package "codex-resources")
        && l.F.pl21_path_dir = Some (join canon_package "codex-path")
    | None -> false
  in
  (* negative: wrong bundle name discovers nothing *)
  let bad = join home "elsewhere/Other.app/Contents/MacOS/codex" in
  mkdirs (Filename.dirname bad);
  write_file bad "";
  let bad_ctx =
    F.install21_from_exe (facts ~macos:true ()) None (Some bad) None
      (Some home)
  in
  check "bundle_executable_preserves_package_layout_and_install_method"
    (method_ok && layout_ok
     && bad_ctx.F.ic21_package_layout = None)

let () =
  let package = temp_dir () in
  let name = "codex-x86_64-pc-windows-msvc.exe" in
  let executable = join package name in
  write_file executable "signed CLI";
  mkdirs (join package "codex-resources");
  mkdirs (join package "codex-path");
  let win = facts ~windows:true () in
  let no_metadata = F.layout21_from_exe win None executable = None in
  let probe entrypoint =
    write_file (join package metadata)
      (Printf.sprintf "{\"layoutVersion\":1,\"entrypoint\":%S}"
         entrypoint);
    F.layout21_from_exe win None executable
  in
  let wrong = probe "other.exe" = None in
  let nested = probe "bin/codex.exe" = None in
  let exact =
    match probe name with
    | Some l ->
        l.F.pl21_package_dir = canon package
        && l.F.pl21_bin_dir = canon package
        && l.F.pl21_resources_dir
           = Some (join (canon package) "codex-resources")
        && l.F.pl21_path_dir = Some (join (canon package) "codex-path")
    | None -> false
  in
  (* negative probes: layoutVersion must be exactly the
     number 1, and the arm is windows-only *)
  write_file (join package metadata)
    (Printf.sprintf "{\"layoutVersion\":1.0,\"entrypoint\":%S}" name);
  let float_version = F.layout21_from_exe win None executable = None in
  write_file (join package metadata)
    (Printf.sprintf "{\"layoutVersion\":2,\"entrypoint\":%S}" name);
  let version_two = F.layout21_from_exe win None executable = None in
  write_file (join package metadata)
    (Printf.sprintf "{\"layoutVersion\":1,\"entrypoint\":%S}" name);
  let unix_arm =
    F.layout21_from_exe (facts ()) None executable = None
  in
  check "winget_root_requires_metadata_for_the_actual_executable"
    (no_metadata && wrong && nested && exact && float_version
     && version_two && unix_arm)

(* ---------- diagnostics ---------- *)

let gauge_value state name =
  List.find_opt
    (fun g -> g.G.gs20_name = name)
    (G.diag20_snapshot_gauges state)
  |> Option.map (fun g -> g.G.gs20_value)

let () =
  let state =
    G.diag20_declare G.diag20_empty ~id:1
      ~name:"diagnostics.tests.guard"
  in
  let state, first = G.diag20_track state 1 in
  let state, second = G.diag20_track state 1 in
  let two = gauge_value state "diagnostics.tests.guard" = Some 2L in
  let state, _first = G.diag20_drop_guard state first in
  let one = gauge_value state "diagnostics.tests.guard" = Some 1L in
  let state, _second = G.diag20_drop_guard state second in
  let zero = gauge_value state "diagnostics.tests.guard" = Some 0L in
  (* negative: decrement saturates and never registers *)
  let fresh =
    G.diag20_declare G.diag20_empty ~id:9 ~name:"diagnostics.tests.fresh"
  in
  let fresh = G.diag20_decrement fresh 9 in
  let unregistered = gauge_value fresh "diagnostics.tests.fresh" = None in
  check "gauge_guards_follow_the_measured_lifetime"
    (two && one && zero && unregistered)

let () =
  let state =
    G.diag20_declare G.diag20_empty ~id:2
      ~name:"diagnostics.tests.registered"
  in
  let state = G.diag20_increment state 2 in
  let state = G.diag20_increment state 2 in
  let statm = read_file "/proc/self/statm" in
  let process =
    G.linux_process_snapshot20 ~id:(Unix.getpid ())
      ~sysconf_page_size:4096L ~statm
  in
  let snapshot = G.diag20_snapshot state process in
  let registered =
    List.filter
      (fun g -> g.G.gs20_name = "diagnostics.tests.registered")
      snapshot.G.ds20_gauges
  in
  let resident_ok =
    match snapshot.G.ds20_process.G.ps20_resident_memory_bytes with
    | Some bytes -> bytes > 0L
    | None -> false
  in
  (* negative process arms *)
  let missing =
    G.linux_process_snapshot20 ~id:1 ~sysconf_page_size:4096L ~statm:None
  in
  let bad_page =
    G.linux_process_snapshot20 ~id:1 ~sysconf_page_size:0L
      ~statm:(Some "100 50 0 0 0 0 0")
  in
  check "snapshot_includes_process_memory_and_registers_gauges_once"
    (snapshot.G.ds20_process.G.ps20_id = Unix.getpid ()
     && List.length registered = 1
     && (List.hd registered).G.gs20_value = 2L
     && resident_ok
     && snapshot.G.ds20_process.G.ps20_physical_footprint_bytes = None
     && missing.G.ps20_resident_memory_bytes = None
     && bad_page.G.ps20_resident_memory_bytes = None)

(* ---------- http-headers-helper ---------- *)

let () =
  let outputs =
    [ "{\"Authorization\": \"secret\", \"Other\": 123}";
      "{\"bad name\": \"secret\"}";
      "{\"Authorization\": \"secret\\r\\nInjected: value\"}";
      "{\"Authorization\": \"secret\", \"authorization\": \"other\"}";
      "{\"Authorization\":\"secret\",\"Authorization\":\"secret\"}";
      "[\"secret\"]";
      "secret" ]
  in
  let contains haystack needle =
    let n = String.length haystack and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub haystack i m = needle || go (i + 1))
    in
    go 0
  in
  let errors_ok =
    List.for_all
      (fun output ->
        match H.parse_headers20 output with
        | Error message -> not (contains message "secret")
        | Ok _ -> false)
      outputs
  in
  let valid_ok =
    match H.parse_headers20 "{\"Authorization\":\"secret\"}" with
    | Ok [ entry ] ->
        entry.H.he20_name = "authorization"
        && entry.H.he20_value.Codex_config
             .Codex_config_http_client_surface.hv_sensitive
        && not
             (contains
                (G.header_map_debug20
                   [ (entry.H.he20_name, entry.H.he20_value) ])
                "secret")
    | _ -> false
  in
  check "invalid_output_does_not_expose_credentials"
    (errors_ok && valid_ok)

let registry =
  [ "code_mode_host_program_prefers_package_resource_over_legacy_binary";
    "code_mode_host_program_uses_package_resource_without_legacy_binary";
    "code_mode_host_program_ignores_resource_directory_and_uses_legacy_binary";
    "detects_standalone_install_from_release_layout";
    "standalone_rg_falls_back_when_resources_are_missing";
    "detects_package_layout_independently_from_install_method";
    "code_mode_host_program_accepts_symlinks_to_files";
    "standalone_package_layout_keeps_standalone_install_method";
    "npm_managed_package_keeps_package_layout";
    "standalone_package_rg_falls_back_when_codex_path_is_missing";
    "bundled_file_lookups_ignore_directories";
    "code_mode_host_program_is_next_to_the_executable_even_when_missing";
    "code_mode_host_program_falls_back_to_its_name_when_executable_is_unknown";
    "package_manager_method_overrides_take_precedence";
    "brew_is_detected_on_macos_prefixes";
    "bundle_executable_preserves_package_layout_and_install_method";
    "winget_root_requires_metadata_for_the_actual_executable";
    "gauge_guards_follow_the_measured_lifetime";
    "snapshot_includes_process_memory_and_registers_gauges_once";
    "invalid_output_does_not_expose_credentials" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d install-context/diagnostics/headers-helper unit cases \
     registered; %d checks executed, %d failures (blocked \
     sub-arms: real windows winget host, macos/windows \
     process-memory syscalls)\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
