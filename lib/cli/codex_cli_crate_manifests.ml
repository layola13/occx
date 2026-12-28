(* Cli round-19 build-manifest semantics
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Rounds 1-18 transcribed the .rs surface of cli/, exec/
   and arg0/.  The remaining files in those three crate
   directories are the build manifests: cli/Cargo.toml
   (158 lines), exec/Cargo.toml (89), arg0/Cargo.toml
   (37), the three BUILD.bazel files (64/11/6),
   cli/build.rs (5) and cli/e2e_benches/codex_help.rs
   (26).  They define what the integrator must reproduce
   for the binary to exist at all: package/lib/bin/test
   target names and paths, dependency + feature surface
   per cfg target, Bazel crate/test/benchmark wiring,
   the one build-script link directive and the one e2e
   benchmark.  Transcribed 1:1 as data + the two small
   bodies (build.rs, bench) as functions.  Nothing built
   or run this round (hard rule).

   Package facts common to all three crates: version,
   edition and license are workspace-inherited
   (version.workspace / edition.workspace /
   license.workspace = true); [lints] workspace = true;
   every [lib] sets doctest = false.  Only cli has a
   build script (build = "build.rs") and a default-run
   ("codex"); only exec sets autotests = false.

   Reuse: ococ manifests carry opencode package names /
   Bun-era deps; nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.  New-write
   share: 100% (manifest entries are upstream data
   copied 1:1). *)

type crate_package = {
  cp_dir : string; (* codex-rs/<dir> *)
  cp_name : string; (* [package] name *)
  cp_lib_name : string;
  cp_lib_path : string;
  cp_default_run : string; (* "" when absent *)
  cp_build_script : string; (* "" when absent *)
  cp_autotests : bool; (* false only where upstream says so *)
}

let crate_packages =
  [
    {
      cp_dir = "cli";
      cp_name = "codex-cli";
      cp_lib_name = "codex_cli";
      cp_lib_path = "src/lib.rs";
      cp_default_run = "codex";
      cp_build_script = "build.rs";
      cp_autotests = true;
    };
    {
      cp_dir = "exec";
      cp_name = "codex-exec";
      cp_lib_name = "codex_exec";
      cp_lib_path = "src/lib.rs";
      cp_default_run = "";
      cp_build_script = "";
      cp_autotests = false;
    };
    {
      cp_dir = "arg0";
      cp_name = "codex-arg0";
      cp_lib_name = "codex_arg0";
      cp_lib_path = "src/lib.rs";
      cp_default_run = "";
      cp_build_script = "";
      cp_autotests = true;
    };
  ]

type crate_target = {
  ct_crate : string;
  ct_kind : string; (* "bin" | "lib" | "test" *)
  ct_name : string;
  ct_path : string;
}

let ct crate kind name path =
  { ct_crate = crate; ct_kind = kind; ct_name = name; ct_path = path }

(* [[bin]] / [lib] / [[test]] targets, manifest order.
   cli additionally gets implicit test targets from
   tests/*.rs (autotests on; round-18 inventory) and the
   e2e_benches bench is Bazel-only (see below). *)
let crate_targets =
  [
    ct "cli" "bin" "codex" "src/main.rs";
    ct "cli" "bin" "logs_client" "src/bin/logs_client.rs";
    ct "cli" "test" "app_server_daemon_package"
      "tests/app_server_daemon/package.rs";
    ct "cli" "lib" "codex_cli" "src/lib.rs";
    ct "exec" "bin" "codex-exec" "src/main.rs";
    ct "exec" "lib" "codex_exec" "src/lib.rs";
    ct "exec" "test" "all" "tests/all.rs";
    ct "arg0" "lib" "codex_arg0" "src/lib.rs";
  ]

type crate_dependency = {
  cd_crate : string;
  cd_section : string; (* exact Cargo.toml table header *)
  cd_name : string;
  cd_spec : string; (* exact right-hand side, whitespace-folded *)
}

let cd crate section name spec =
  { cd_crate = crate; cd_section = section; cd_name = name; cd_spec = spec }

(* Every dependency entry of the three manifests, in
   manifest order, including target-cfg and dev sections.
   Feature lists are part of cd_spec verbatim. *)
let crate_dependencies =
  [
    cd "cli" "[dependencies]" "base64" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-process" "{ workspace = true }";
    cd "cli" "[dependencies]" "anyhow" "{ workspace = true }";
    cd "cli" "[dependencies]" "chrono" "{ workspace = true }";
    cd "cli" "[dependencies]" "clap" "{ workspace = true, features = [\"derive\", \"env\"] }";
    cd "cli" "[dependencies]" "clap_complete" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-app-server" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-app-server-daemon" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-app-server-protocol" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-app-server-test-client" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-arg0" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-build-info" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-api" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-cloud-config" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-cli" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-config" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-core" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-core-plugins" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-history" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-home" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-http-client" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-exec" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-exec-server" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-exec-server-cli" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-execpolicy" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-extension-api" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-features" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-multi-env-copy-file" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-git-attribution" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-git-utils" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-install-context" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-login" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-memories-write" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-mcp" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-model-provider" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-models-manager" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-plugin" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-protocol" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-responses-api-proxy" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-tcp-tunnel" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-rmcp-client" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-rollout" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-rollout-trace" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-sandboxing" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-skills-extension" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-state" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-terminal-detection" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-thread-store" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-tui" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-uds" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-absolute-path" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-path" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-path-uri" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-utils-redacted-string" "{ workspace = true }";
    cd "cli" "[dependencies]" "codex-websocket-auth" "{ workspace = true }";
    cd "cli" "[dependencies]" "crossterm" "{ workspace = true, features = [\"event-stream\"] }";
    cd "cli" "[dependencies]" "filedescriptor" "\"0.8.3\"";
    cd "cli" "[dependencies]" "futures" "{ workspace = true }";
    cd "cli" "[dependencies]" "http" "{ workspace = true }";
    cd "cli" "[dependencies]" "libc" "{ workspace = true }";
    cd "cli" "[dependencies]" "os_info" "{ workspace = true }";
    cd "cli" "[dependencies]" "owo-colors" "{ workspace = true }";
    cd "cli" "[dependencies]" "regex-lite" "{ workspace = true }";
    cd "cli" "[dependencies]" "serde" "{ workspace = true, features = [\"derive\"] }";
    cd "cli" "[dependencies]" "serde_json" "{ workspace = true }";
    cd "cli" "[dependencies]" "sqlx" "{ workspace = true }";
    cd "cli" "[dependencies]" "supports-color" "{ workspace = true }";
    cd "cli" "[dependencies]" "sys-locale" "{ workspace = true }";
    cd "cli" "[dependencies]" "tempfile" "{ workspace = true }";
    cd "cli" "[dependencies]" "tokio" "{ workspace = true, features = [ \"fs\", \"io-std\", \"io-util\", \"macros\", \"net\", \"process\", \"rt-multi-thread\", \"signal\", \"sync\", \"time\",] }";
    cd "cli" "[dependencies]" "toml" "{ workspace = true }";
    cd "cli" "[dependencies]" "tracing" "{ workspace = true }";
    cd "cli" "[dependencies]" "tracing-appender" "{ workspace = true }";
    cd "cli" "[dependencies]" "tracing-subscriber" "{ workspace = true }";
    cd "cli" "[dependencies]" "unicode-segmentation" "{ workspace = true }";
    cd "cli" "[dependencies]" "url" "{ workspace = true }";
    cd "cli" "[dependencies]" "which" "{ workspace = true }";
    cd "cli" "[target.'cfg(target_os = \"linux\")'.dependencies]" "codex-network-proxy" "{ workspace = true }";
    cd "cli" "[target.'cfg(target_os = \"linux\")'.dependencies]" "uuid" "{ workspace = true, features = [\"v4\"] }";
    cd "cli" "[target.'cfg(all(target_os = \"linux\", target_env = \"musl\", any(target_arch = \"x86_64\", target_arch = \"aarch64\")))'.dependencies]" "tikv-jemallocator" "{ workspace = true }";
    cd "cli" "[target.'cfg(target_os = \"windows\")'.dependencies]" "codex_windows_sandbox" "{ package = \"codex-windows-sandbox\", path = \"../windows-sandbox-rs\" }";
    cd "cli" "[target.'cfg(target_os = \"windows\")'.dependencies]" "windows-sys" "{ workspace = true, features = [ \"Win32_Foundation\", \"Win32_Storage_Packaging_Appx\", \"Win32_System_Console\", \"Win32_System_Threading\",] }";
    cd "cli" "[dev-dependencies]" "app_test_support" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "assert_cmd" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "assert_matches" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "codex-app-server-client" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "codex-utils-cargo-bin" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "codex-utils-pty" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "core_test_support" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "flate2" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "insta" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "jsonwebtoken" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "predicates" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "pretty_assertions" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "sha2" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "tar" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "tokio-tungstenite" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "vt100" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "wiremock" "{ workspace = true }";
    cd "cli" "[dev-dependencies]" "zstd" "{ workspace = true }";
    cd "exec" "[dependencies]" "anyhow" "{ workspace = true }";
    cd "exec" "[dependencies]" "clap" "{ workspace = true, features = [\"derive\"] }";
    cd "exec" "[dependencies]" "codex-arg0" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-app-server-client" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-app-server-protocol" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-cloud-config" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-config" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-core" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-exec-server" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-features" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-feedback" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-git-utils" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-history" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-login" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-model-provider-info" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-otel" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-protocol" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-rollout" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-user-input" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-utils-absolute-path" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-utils-cli" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-utils-oss" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-utils-path-uri" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-utils-sandbox-summary" "{ workspace = true }";
    cd "exec" "[dependencies]" "codex-worktree" "{ workspace = true }";
    cd "exec" "[dependencies]" "owo-colors" "{ workspace = true }";
    cd "exec" "[dependencies]" "serde" "{ workspace = true, features = [\"derive\"] }";
    cd "exec" "[dependencies]" "serde_json" "{ workspace = true }";
    cd "exec" "[dependencies]" "supports-color" "{ workspace = true }";
    cd "exec" "[dependencies]" "tokio" "{ workspace = true, features = [ \"io-std\", \"macros\", \"process\", \"rt-multi-thread\", \"signal\",] }";
    cd "exec" "[dependencies]" "tracing" "{ workspace = true, features = [\"log\"] }";
    cd "exec" "[dependencies]" "tracing-subscriber" "{ workspace = true, features = [\"env-filter\"] }";
    cd "exec" "[dependencies]" "ts-rs" "{ workspace = true, features = [ \"uuid-impl\", \"serde-json-impl\", \"no-serde-warnings\",] }";
    cd "exec" "[dependencies]" "uuid" "{ workspace = true }";
    cd "exec" "[target.'cfg(unix)'.dependencies]" "rustix" "{ workspace = true, features = [\"event\"] }";
    cd "exec" "[dev-dependencies]" "assert_cmd" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "codex-apply-patch" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "codex-utils-cargo-bin" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "core_test_support" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "insta" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "libc" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "opentelemetry" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "opentelemetry_sdk" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "predicates" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "pretty_assertions" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "tempfile" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "tracing-opentelemetry" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "uuid" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "walkdir" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "wiremock" "{ workspace = true }";
    cd "exec" "[dev-dependencies]" "zstd" "{ workspace = true }";
    cd "arg0" "[dependencies]" "anyhow" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-apply-patch" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-async-utils" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-exec-server" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-install-context" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-linux-sandbox" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-sandboxing" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-utils-absolute-path" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-utils-home-dir" "{ workspace = true }";
    cd "arg0" "[dependencies]" "codex-utils-pty" "{ workspace = true }";
    cd "arg0" "[dependencies]" "dotenvy" "{ workspace = true }";
    cd "arg0" "[dependencies]" "tempfile" "{ workspace = true }";
    cd "arg0" "[dependencies]" "tokio" "{ workspace = true, features = [\"rt-multi-thread\"] }";
    cd "arg0" "[target.'cfg(windows)'.dependencies]" "codex-windows-sandbox" "{ workspace = true }";
    cd "arg0" "[target.'cfg(windows)'.dependencies]" "pathdiff" "{ workspace = true }";
    cd "arg0" "[dev-dependencies]" "codex-utils-cargo-bin" "{ workspace = true }";
    cd "arg0" "[dev-dependencies]" "insta" "{ workspace = true }";
    cd "arg0" "[dev-dependencies]" "pretty_assertions" "{ workspace = true }";
  ]

let dependencies_of crate =
  List.filter (fun d -> d.cd_crate = crate) crate_dependencies

let dependencies_in_section crate section =
  List.filter
    (fun d -> d.cd_crate = crate && d.cd_section = section)
    crate_dependencies

(* Dependency sections present per crate, manifest order
   of first appearance. *)
let dependency_sections crate =
  let rec go seen = function
    | [] -> List.rev seen
    | d :: rest ->
        if List.mem d.cd_section seen then go seen rest
        else go (d.cd_section :: seen) rest
  in
  go [] (dependencies_of crate)

(* cli/Cargo.toml [package.metadata.cargo-shear]:
   ignored-paths = ["e2e_benches/*.rs"] -- the bench
   sources are intentionally Bazel-only macrobenchmarks
   rather than Cargo targets, so cargo-shear must not
   flag divan / codex-utils-cargo-bin as unused. *)
let cargo_shear_ignored_paths_cli = [ "e2e_benches/*.rs" ]

(* ---- BUILD.bazel semantics ---- *)

type bazel_crate = {
  bc_dir : string;
  bc_name : string; (* codex_rust_crate name *)
  bc_crate_name : string;
  bc_notes : string list;
}

let bazel_crates =
  [
    {
      bc_dir = "cli";
      bc_name = "cli";
      bc_crate_name = "codex_cli";
      bc_notes =
        [
          "binaries_with_build_commit = [\"codex\"]";
          "extra_binaries = [\"//codex-rs/bwrap:bwrap\"]";
          "integration_test_tags cli-sandbox_cloud_config-test = [\"local\"] (outer sandbox double bind-mount must be rejected by the CLI Linux sandbox)";
          "linux_python_tests = [\"cli-exec_mcp_shutdown-test\"]";
          "rustc_flags_extra = MACOS_WEBRTC_RUSTC_LINK_FLAGS";
          "test_data_extra = glob([\"src/**/snapshots/**\"])";
          "release_binary(binary = \":codex\")";
          "multiplatform_binaries(name = \"codex\")";
          "codex_e2e_benchmark(name = \"codex-help\", binaries = [\":codex\"])";
        ];
    };
    {
      bc_dir = "exec";
      bc_name = "exec";
      bc_crate_name = "codex_exec";
      bc_notes =
        [
          "integration_compile_data_extra = [\"tests/fixtures/apply_patch_freeform_final.txt\"]";
          "test_shard_counts { \"exec-all-test\": 8 }";
          "test_tags = [\"no-sandbox\"]";
        ];
    };
    {
      bc_dir = "arg0";
      bc_name = "arg0";
      bc_crate_name = "codex_arg0";
      bc_notes = [ "plain codex_rust_crate, no extras" ];
    };
  ]

(* cli/BUILD.bazel rust_test cli-app_server_daemon_package-test:
   real installation copies a full debug package, so it
   runs after other Bazel tests on the CI runner. *)
let bazel_daemon_package_test =
  [
    ("name", "cli-app_server_daemon_package-test");
    ("timeout", "long");
    ("srcs", "tests/app_server_daemon/package.rs + support.rs");
    ("args", "--test-threads=1");
    ("crate_name", "app_server_daemon_package");
    ("crate_root", "tests/app_server_daemon/package.rs");
    ("data", ":codex");
    ("env CARGO_BIN_EXE_codex", "$(rlocationpath :codex)");
    ("rustc_env BAZEL_PACKAGE", "codex-rs/cli");
    ("tags", "exclusive");
    ("target_compatible_with", "linux/macos only, else @platforms//:incompatible");
    ("deps", "all_crate_deps(normal = True, normal_dev = True)");
  ]

(* ---- cli/build.rs body, 1:1 ---- *)

(* fn main() { if CARGO_CFG_TARGET_OS == "macos" {
     println!("cargo:rustc-link-arg=-ObjC"); } }
   No rerun-if directives: cargo defaults apply. *)
let build_rs_directives ~cargo_cfg_target_os =
  if cargo_cfg_target_os = Some "macos" then
    [ "cargo:rustc-link-arg=-ObjC" ]
  else []

(* ---- cli/e2e_benches/codex_help.rs body, 1:1 ---- *)

(* divan benchmark, Bazel-only: resolves the codex binary
   through codex_utils_cargo_bin::cargo_bin("codex")
   (expect "codex binary should be available through
   Bazel runfiles"), then bench_local spawns
   `codex --help`, captures output (expect
   "codex --help should run") and asserts success
   ("codex --help should succeed").  Sample shape is
   part of the definition: sample_count = 20,
   sample_size = 1 -- a cheap deterministic invocation
   exercising the Bazel e2e benchmark path. *)
type e2e_bench = {
  eb_name : string;
  eb_sample_count : int;
  eb_sample_size : int;
  eb_argv : string list;
  eb_expect_binary : string;
  eb_expect_run : string;
  eb_assert_success : string;
}

let codex_help_bench =
  {
    eb_name = "codex_help";
    eb_sample_count = 20;
    eb_sample_size = 1;
    eb_argv = [ "--help" ];
    eb_expect_binary =
      "codex binary should be available through Bazel runfiles";
    eb_expect_run = "codex --help should run";
    eb_assert_success = "codex --help should succeed";
  }

let manifests19_goldens_check () =
  [
    ("3 crate packages", List.length crate_packages = 3);
    ("8 explicit targets", List.length crate_targets = 8);
    ( "169 dependency entries",
      List.length crate_dependencies = 169 );
    ("100 cli dependencies", List.length (dependencies_of "cli") = 100);
    ("51 exec dependencies", List.length (dependencies_of "exec") = 51);
    ("18 arg0 dependencies", List.length (dependencies_of "arg0") = 18);
    ( "cli default-run codex, exec autotests off",
      (List.nth crate_packages 0).cp_default_run = "codex"
      && not (List.nth crate_packages 1).cp_autotests );
    ( "build.rs macos directive",
      build_rs_directives ~cargo_cfg_target_os:(Some "macos")
      = [ "cargo:rustc-link-arg=-ObjC" ]
      && build_rs_directives ~cargo_cfg_target_os:(Some "linux") = []
      && build_rs_directives ~cargo_cfg_target_os:None = [] );
    ( "bench sample shape 20x1 --help",
      codex_help_bench.eb_sample_count = 20
      && codex_help_bench.eb_sample_size = 1
      && codex_help_bench.eb_argv = [ "--help" ] );
    ( "every dependency has a section and spec",
      List.for_all
        (fun d -> d.cd_section <> "" && d.cd_spec <> "")
        crate_dependencies );
  ]
