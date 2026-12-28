(* Crate goldens + differential scan registry expansion for
   the home-directory / JSON-value / approval-preset bodies,
   plus the resident filename-norm scan.

   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network (hard
   instruction to 2026-12-24 07:36 CST).  Computed goldens
   run over the new bodies; pending entries name the exact
   capture that closes them and never pass.  The scan
   expansion adds cfg-145..cfg-169; cfg-145 is the resident
   filename-norm item (user instruction): every round
   re-scans this directory's filenames for serial / index /
   non-semantic names (roundNN, _rNN, precisionNN, liveNN,
   _2, part1, v2, tail, longtail, deep, misc, extra and the
   like) and renames any residue to a true semantic class /
   module name before other work.

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): registry types and validation
   from Codex_config_differential_scan, merged registry from
   Codex_config_scan_features, precomputed registry/gate from
   Codex_config_pac_javascript_interpreter, bodies from
   Codex_config_home_directory,
   Codex_config_json_value_conversion and
   Codex_config_approval_presets. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanFeatures = Codex_config_scan_features
module HomeDirectory = Codex_config_home_directory
module JsonValues = Codex_config_json_value_conversion
module ApprovalPresets = Codex_config_approval_presets

let scan_home_json_values_coverage =
  [ ("filename norm scan (resident)",
     "cfg-145: no serial/index/non-semantic filenames");
    ("scan registry expansion",
     "cfg-145..cfg-169 surfaces, methods, skew");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "169 entries, unique ids, census by method");
    ("crate goldens home/json/presets",
     "computed over new bodies; pending never passes") ]

(* ---------- resident filename-norm scan (cfg-145) ---------- *)

(* A filename is non-normative when any underscore-separated
   component is a serial/index token or a vague filler word,
   or the stem ends in a bare number.  Algorithm names that
   carry digits as part of their identity (ed448, x448,
   secp521, zstd, idna, mcp, tui) are semantic and pass. *)
let filename_vague_components =
  [ "tail"; "longtail"; "deep"; "misc"; "extra"; "live";
    "body"; "effects"; "interp"; "surface"; "fields";
    "state"; "types"; "layer"; "cloud"; "thread";
    "injection"; "bundle"; "exec"; "precision"; "goldens";
    "part"; "round"; "miscellaneous"; "aux"; "util"; "utils";
    "helper"; "helpers"; "common"; "shared"; "new"; "old";
    "temp"; "tmp" ]

let filename_component_is_serial component =
  let n = String.length component in
  let all_digits s =
    s <> ""
    && (let rec go i =
          i >= String.length s
          || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
        in
        go 0)
  in
  (* r14 / v2 / part1 / round3 / live9 / precision2 style:
     letters followed by trailing digits, where the letter
     part is not a known algorithm name *)
  let split = ref n in
  while
    !split > 0
    && component.[!split - 1] >= '0'
    && component.[!split - 1] <= '9'
  do
    decr split
  done;
  let letters = String.sub component 0 !split in
  let digits = String.sub component !split (n - !split) in
  all_digits component
  || (digits <> ""
      && List.mem letters
           [ "r"; "v"; "part"; "round"; "live"; "precision";
             "goldens"; "scan"; "deep"; "tail"; "extra" ])

let filename_is_normative filename =
  let stem =
    match String.rindex_opt filename '.' with
    | Some i -> String.sub filename 0 i
    | None -> filename
  in
  let components = String.split_on_char '_' stem in
  (* the final component alone may be a vague word only when
     it is the whole distinguishing suffix; compound semantic
     names ending in e.g. _state after a qualifier pass via
     the qualifier check below *)
  let rec check = function
    | [] -> true
    | [ last ] ->
        not (filename_component_is_serial last)
        && not
             (List.mem last filename_vague_components
              && List.length components <= 3)
    | component :: rest ->
        not (filename_component_is_serial component)
        && check rest
  in
  check components

let filename_norm_violations filenames =
  List.filter (fun f -> not (filename_is_normative f)) filenames

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_none = DifferentialScan.skew_none
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_home_json =
  [ entry "cfg-145"
      "filename norm scan (resident, every round)"
      "occx/lib/config directory listing"
      "Codex_config_scan_home_json_values"
      DifferentialScan.Method_state_compare skew_none;
    entry "cfg-146" "find_codex_home CODEX_HOME missing/file errors"
      "utils/home-dir/src/lib.rs"
      "Codex_config_home_directory"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-147" "find_codex_home canonicalize + default .codex"
      "utils/home-dir/src/lib.rs"
      "Codex_config_home_directory"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-148" "dirs::home_dir platform arms"
      "utils/home-dir/src/lib.rs (dirs crate)"
      "Codex_config_home_directory"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-149" "CODEX_HOME Debug quoting in error wording"
      "utils/home-dir/src/lib.rs (std Debug)"
      "Codex_config_home_directory"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-150" "normalize_system_aliases top-level symlink"
      "utils/absolute-path/src/system_aliases.rs"
      "Codex_config_home_directory"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-151" "normalize_system_aliases missing/non-symlink"
      "utils/absolute-path/src/system_aliases.rs"
      "Codex_config_home_directory"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-152" "json_to_toml null/bool/number arms"
      "utils/json-to-toml/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-153" "json_to_toml nested object/array wire order"
      "utils/json-to-toml/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-154" "json number u64/f64 fallback spelling"
      "utils/json-to-toml/src/lib.rs (serde_json Number)"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-155" "json equality key order + formatting"
      "utils/json-equality/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-156" "json equality exact decimal + sign of zero"
      "utils/json-equality/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-157" "json equality repeated-key ambiguity"
      "utils/json-equality/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-158" "json equality depth cap boundary"
      "utils/json-equality/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-159" "redacted string Debug + transparent serde"
      "utils/redacted-string/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-160" "serde redacted string placeholder serialize"
      "utils/redacted-string/src/lib.rs"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-161" "cached string interning pointer sharing"
      "utils/cached-str/src/lib.rs (string_cache)"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-162" "cached string inline capacity boundary"
      "utils/cached-str/src/lib.rs (string_cache)"
      "Codex_config_json_value_conversion"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-163" "approval presets list + wording"
      "utils/approval-presets/src/lib.rs"
      "Codex_config_approval_presets"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-164" "approval preset active-profile lookup"
      "utils/approval-presets/src/lib.rs"
      "Codex_config_approval_presets"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-165" "approval preset TUI/MCP rendering"
      "utils/approval-presets/src/lib.rs (consumers)"
      "Codex_config_approval_presets"
      DifferentialScan.Method_pty skew_oracle_older;
    entry "cfg-166" "config path home expansion vs CODEX_HOME"
      "utils/path-uri/src/config_path.rs, utils/home-dir"
      "Codex_config_path_and_shell_env/Codex_config_home_directory"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-167" "shell environment policy conversion"
      "config/src/shell_environment_policy.rs"
      "Codex_config_path_and_shell_env"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-168" "project trust lookup active project"
      "config/src/project_trust.rs"
      "Codex_config_path_and_shell_env"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-169" "profile migration + validate_client_config"
      "config/src/loader/mod.rs, profile_toml.rs"
      "Codex_config_path_and_shell_env"
      DifferentialScan.Method_oracle_bytes skew_oracle_older ]

type scan_detail_home_json = {
  detail_id : string;
  detail_command : string;
  detail_input : string;
  detail_expected : string;
}

let differential_scan_detail_home_json =
  let detail id command input expected =
    { detail_id = id; detail_command = command;
      detail_input = input; detail_expected = expected }
  in
  [ detail "cfg-145" "ls occx/lib/config/*.ml each round"
      "full filename list; serial/index/vague suffix probe"
      "zero violations; residue renamed semantically first";
    detail "cfg-146" "oracle with CODEX_HOME missing/file"
      "CODEX_HOME=/nonexistent; CODEX_HOME=<regular file>"
      "NotFound/InvalidInput wording byte-exact";
    detail "cfg-147" "oracle with CODEX_HOME symlink dir; unset"
      "symlinked dir; empty CODEX_HOME; unset CODEX_HOME"
      "canonical path; ~/.codex default without creation";
    detail "cfg-148" "macOS/Windows home capture"
      "no HOME, passwd-only, Windows profile env combos"
      "home_dir result per platform arm";
    detail "cfg-149" "pinned std Debug quoting capture"
      "CODEX_HOME with quote/backslash/control/non-UTF8"
      "Debug escape bytes in error wording";
    detail "cfg-150" "macOS /tmp alias capture"
      "/tmp/x, /private/tmp/x, missing descendant"
      "only top-level resolved, suffix spelling kept";
    detail "cfg-151" "harness alias facts matrix"
      "missing top, regular top, metadata error kinds"
      "unchanged vs propagated error per arm";
    detail "cfg-152" "pinned json_to_toml scalars"
      "null, true, 123, 1.25, -0, 1e2"
      "empty string / bool / integer / float arms";
    detail "cfg-153" "pinned json_to_toml nested"
      "object key order, nested arrays, empty containers"
      "table/array shape and order preserved";
    detail "cfg-154" "pinned serde_json Number fallback"
      "u64 max, i64 min-1, 1e400 spelling"
      "float or Display-string arm per magnitude";
    detail "cfg-155" "pinned equivalent formatting"
      "reordered keys, whitespace, escaped key spellings"
      "equivalent true; value change false";
    detail "cfg-156" "pinned equivalent decimals"
      "0.0120 vs 12e-3, -0 vs 0, huge exponent"
      "exact equal, sign-zero unequal, decline unequal";
    detail "cfg-157" "pinned equivalent repeated keys"
      "in-order repeats, diverged repeats, missing key"
      "prefix repeats equal, ambiguous repeats unequal";
    detail "cfg-158" "pinned equivalent depth boundary"
      "nesting at 63/64/65, byte-identical deep text"
      "cap behaviour per depth";
    detail "cfg-159" "pinned redacted string serde/debug"
      "serialize, deserialize, Debug format"
      "transparent wire, <redacted> debug";
    detail "cfg-160" "pinned serde redacted serialize"
      "any inner value incl. empty"
      "always [redacted] on the wire";
    detail "cfg-161" "pinned cached str sharing"
      "long string decode twice + clone, ptr equality"
      "shared storage, plain string wire";
    detail "cfg-162" "pinned cached str inline boundary"
      "lengths around inline capacity, multibyte"
      "is_inline flip point byte-exact";
    detail "cfg-163" "oracle approval preset surface"
      "preset list in TUI/MCP config dump"
      "ids, labels, descriptions, order verbatim";
    detail "cfg-164" "harness active profile lookup"
      "three built-in ids, extends set, unknown id"
      "profile kind or None per arm";
    detail "cfg-165" "PTY approval preset picker"
      "open picker, cycle presets"
      "rendered labels/descriptions + applied policy";
    detail "cfg-166" "oracle config path expansion"
      "~/, ${HOME}/, relative path in config values"
      "tilde expands, env spelling rejected where absolute";
    detail "cfg-167" "harness shell env policy"
      "inherit/all/none, include/exclude patterns"
      "converted env map per policy arm";
    detail "cfg-168" "harness project trust lookup"
      "nested project dirs, trust levels"
      "active project selection per lookup";
    detail "cfg-169" "oracle legacy profile migration"
      "profile-v2 conflict, invalid client config"
      "migration decision + validation wording" ]

let scan_expansion_home_json_count =
  List.length differential_scan_expansion_home_json

let differential_scan_registry_home_json =
  ScanFeatures.differential_scan_registry_r21
  @ differential_scan_expansion_home_json

let scan_registry_home_json_count =
  List.length differential_scan_registry_home_json

let scan_registry_home_json_validate () =
  DifferentialScan.scan_registry_validate
    differential_scan_registry_home_json

let scan_registry_home_json_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_home_json) ))
    [ DifferentialScan.Method_oracle_bytes;
      DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse;
      DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered_home_json id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_home_json

let scan_detail_home_json_complete () =
  List.length differential_scan_detail_home_json
  = scan_expansion_home_json_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.detail_id = e.DifferentialScan.ds_id)
              differential_scan_detail_home_json)
         = 1)
       differential_scan_expansion_home_json
  && List.for_all
       (fun d ->
         d.detail_command <> "" && d.detail_input <> ""
         && d.detail_expected <> "")
       differential_scan_detail_home_json

(* ---------- pending differentials ---------- *)

type pending_home_json = {
  pending_id : string;
  pending_surface : string;
  pending_scan_id : string;
  pending_capture : string;
}

let pending_differentials_home_json =
  [ { pending_id = "home-dir-platform-arms";
      pending_surface = "dirs::home_dir passwd/Windows arms";
      pending_scan_id = "cfg-148";
      pending_capture =
        "macOS/Windows capture: HOME unset, profile env set" };
    { pending_id = "codex-home-debug-escapes";
      pending_surface = "Rust Debug escape table in CODEX_HOME errors";
      pending_scan_id = "cfg-149";
      pending_capture =
        "pinned std: quote/backslash/control/grapheme values" };
    { pending_id = "system-alias-macos-tmp";
      pending_surface = "macOS /tmp -> /private/tmp alias bytes";
      pending_scan_id = "cfg-150";
      pending_capture =
        "macOS host: alias, suffix and missing-descendant cases" };
    { pending_id = "json-number-fallback-spelling";
      pending_surface = "serde_json u64/f64 Display at fallback arm";
      pending_scan_id = "cfg-154";
      pending_capture =
        "pinned serde_json: u64 max, overflow exponent spellings" };
    { pending_id = "json-equality-depth-boundary";
      pending_surface = "equivalent() depth-64 boundary behaviour";
      pending_scan_id = "cfg-158";
      pending_capture =
        "pinned json-equality: nesting 63/64/65 comparisons" };
    { pending_id = "cached-str-inline-capacity";
      pending_surface = "string_cache DefaultAtom inline capacity";
      pending_scan_id = "cfg-162";
      pending_capture =
        "pinned string_cache: is_inline flip length, static atoms" };
    { pending_id = "approval-preset-rendering";
      pending_surface = "preset picker rendering TUI/MCP";
      pending_scan_id = "cfg-165";
      pending_capture = "PTY capture of preset picker frames" };
    { pending_id = "filename-norm-residue";
      pending_surface =
        "resident filename scan over all occx lines (cross-line)";
      pending_scan_id = "cfg-145";
      pending_capture =
        "coordinator scan of every lib directory each round" } ]

(* ---------- computed goldens ---------- *)

let precomputed_goldens_home_json =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "filename-norm-scan"
      "serial/index/vague filename probes"
      "filename-norm-shape" "user filename instruction";
    entry "find-codex-home-env"
      "missing/file/dir/canonicalize error arms"
      "codex-home-env-shape" "utils/home-dir/src/lib.rs";
    entry "find-codex-home-default"
      "empty/unset env, home present/absent"
      "codex-home-default-shape" "utils/home-dir/src/lib.rs";
    entry "normalize-system-aliases"
      "symlink/missing/non-symlink/error top-level arms"
      "system-alias-shape"
      "utils/absolute-path/src/system_aliases.rs";
    entry "json-to-toml-scalars"
      "null/bool/int/float/string arms"
      "json-to-toml-shape" "utils/json-to-toml/src/lib.rs";
    entry "json-to-toml-nested"
      "nested object/array order"
      "json-to-toml-nested-shape"
      "utils/json-to-toml/src/lib.rs";
    entry "json-equality-order"
      "key order, formatting, escaped keys"
      "json-equality-order-shape"
      "utils/json-equality/src/lib.rs";
    entry "json-equality-decimal"
      "exact decimal, sign of zero, huge exponent"
      "json-equality-decimal-shape"
      "utils/json-equality/src/lib.rs";
    entry "json-equality-repeated-keys"
      "prefix repeats vs ambiguous repeats"
      "json-equality-repeated-shape"
      "utils/json-equality/src/lib.rs";
    entry "redacted-strings"
      "debug, transparent and placeholder serialize"
      "redacted-shape" "utils/redacted-string/src/lib.rs";
    entry "cached-string-sharing"
      "interned long strings, inline short strings"
      "cached-str-shape" "utils/cached-str/src/lib.rs";
    entry "approval-presets"
      "preset census, wording, active-profile lookup"
      "approval-presets-shape"
      "utils/approval-presets/src/lib.rs";
    entry "scan-expansion-home-json"
      "cfg-145..cfg-169 merged registry 169 + details"
      "scan-home-json-shape" "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.pending_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.pending_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.pending_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.pending_scan_id })
      pending_differentials_home_json

let home_facts_probe metadata canonicalize home =
  { HomeDirectory.metadata;
    HomeDirectory.canonicalize;
    HomeDirectory.home_dir = (fun () -> home);
    HomeDirectory.from_absolute_path =
      HomeDirectory.default_from_absolute_path }

let precomputed_actual_home_json entry =
  match entry.Interp.pe_id with
  | "filename-norm-scan" ->
      if
        filename_norm_violations
          [ "codex_config_r14_crypto.ml";
            "codex_config_live.ml"; "codex_config_longtail.ml";
            "codex_config_precision2.ml"; "codex_foo_part1.ml";
            "codex_bar_v2.ml"; "codex_baz_2.ml";
            "codex_config_misc.ml" ]
        = [ "codex_config_r14_crypto.ml";
            "codex_config_live.ml"; "codex_config_longtail.ml";
            "codex_config_precision2.ml"; "codex_foo_part1.ml";
            "codex_bar_v2.ml"; "codex_baz_2.ml";
            "codex_config_misc.ml" ]
        && filename_norm_violations
             [ "codex_config_tls_crypto.ml";
               "codex_config_ed448_variants.ml";
               "codex_config_layer_stack_state.ml";
               "codex_config_scan_home_json_values.ml";
               "codex_toml.ml" ]
           = []
      then "filename-norm-shape"
      else "filename-norm-mismatch"
  | "find-codex-home-env" ->
      let missing =
        home_facts_probe
          (fun _ ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_not_found "os error 2"))
          (fun p -> Ok p) (Some "/home/u")
      in
      let file =
        home_facts_probe (fun _ -> Ok false) (fun p -> Ok p)
          (Some "/home/u")
      in
      let dir =
        home_facts_probe (fun _ -> Ok true)
          (fun _ -> Ok "/real/codex-home") (Some "/home/u")
      in
      let canon_fail =
        home_facts_probe (fun _ -> Ok true)
          (fun _ ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_permission_denied "denied"))
          (Some "/home/u")
      in
      let message_of = function
        | Error e -> (e.HomeDirectory.kind, e.HomeDirectory.message)
        | Ok _ -> (HomeDirectory.Kind_other, "")
      in
      if
        message_of
          (HomeDirectory.find_codex_home_from_env missing
             (Some "/nope"))
        = ( HomeDirectory.Kind_not_found,
            "CODEX_HOME points to \"/nope\", but that path \
             does not exist" )
        && message_of
             (HomeDirectory.find_codex_home_from_env file
                (Some "/tmp/f"))
           = ( HomeDirectory.Kind_invalid_input,
               "CODEX_HOME points to \"/tmp/f\", but that path \
                is not a directory" )
        && HomeDirectory.find_codex_home_from_env dir
             (Some "/link")
           = Ok "/real/codex-home"
        && (match
              HomeDirectory.find_codex_home_from_env canon_fail
                (Some "/link")
            with
            | Error e ->
                e.HomeDirectory.kind
                = HomeDirectory.Kind_permission_denied
            | Ok _ -> false)
      then "codex-home-env-shape"
      else "codex-home-env-mismatch"
  | "find-codex-home-default" ->
      let facts home =
        home_facts_probe (fun _ -> Ok true) (fun p -> Ok p) home
      in
      if
        HomeDirectory.find_codex_home_from_env
          (facts (Some "/home/u")) None
        = Ok "/home/u/.codex"
        && HomeDirectory.find_codex_home_from_env
             (facts (Some "/home/u")) (Some "")
           = Ok "/home/u/.codex"
        && (match
              HomeDirectory.find_codex_home_from_env
                (facts None) None
            with
            | Error e ->
                e.HomeDirectory.kind
                = HomeDirectory.Kind_not_found
                && e.HomeDirectory.message
                   = "Could not find home directory"
            | Ok _ -> false)
      then "codex-home-default-shape"
      else "codex-home-default-mismatch"
  | "normalize-system-aliases" ->
      let facts meta canon =
        { HomeDirectory.symlink_metadata = meta;
          HomeDirectory.canonicalize = canon;
          HomeDirectory.from_absolute_path =
            HomeDirectory.default_from_absolute_path }
      in
      let symlink =
        facts
          (fun _ -> Ok HomeDirectory.Symlink)
          (fun _ -> Ok "/private/tmp")
      in
      let plain =
        facts
          (fun _ -> Ok HomeDirectory.Not_symlink)
          (fun p -> Ok p)
      in
      let missing =
        facts
          (fun _ ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_not_found "os error 2"))
          (fun p -> Ok p)
      in
      if
        HomeDirectory.normalize_system_aliases symlink
          "/tmp/work/x"
        = Ok "/private/tmp/work/x"
        && HomeDirectory.normalize_system_aliases plain "/tmp/x"
           = Ok "/tmp/x"
        && HomeDirectory.normalize_system_aliases missing
             "/nope/x"
           = Ok "/nope/x"
        && HomeDirectory.normalize_system_aliases symlink "/"
           = Ok "/"
        && HomeDirectory.top_level_component "/a/b/c" = Some "/a"
      then "system-alias-shape"
      else "system-alias-mismatch"
  | "json-to-toml-scalars" ->
      if
        JsonValues.json_to_toml JsonValues.Json_null
        = Codex_toml.String ""
        && JsonValues.json_to_toml (JsonValues.Json_bool false)
           = Codex_toml.Boolean false
        && JsonValues.json_to_toml
             (JsonValues.Json_number "123")
           = Codex_toml.Integer 123L
        && JsonValues.json_to_toml
             (JsonValues.Json_number "1.25")
           = Codex_toml.Float 1.25
        && JsonValues.json_to_toml
             (JsonValues.Json_string "s")
           = Codex_toml.String "s"
      then "json-to-toml-shape"
      else "json-to-toml-mismatch"
  | "json-to-toml-nested" ->
      let value =
        JsonValues.Json_object
          [ ( "outer",
              JsonValues.Json_object
                [ ("inner", JsonValues.Json_number "2") ] );
            ( "list",
              JsonValues.Json_array
                [ JsonValues.Json_bool true;
                  JsonValues.Json_number "1" ] ) ]
      in
      if
        JsonValues.json_to_toml value
        = Codex_toml.Table
            [ ( "outer",
                Codex_toml.Table
                  [ ("inner", Codex_toml.Integer 2L) ] );
              ( "list",
                Codex_toml.Array
                  [ Codex_toml.Boolean true;
                    Codex_toml.Integer 1L ] ) ]
      then "json-to-toml-nested-shape"
      else "json-to-toml-nested-mismatch"
  | "json-equality-order" ->
      if
        JsonValues.json_equivalent "{\"a\":1,\"b\":[2,3]}"
          "{ \"b\" : [ 2 , 3 ] , \"a\" : 1 }"
        && JsonValues.json_equivalent "{\"a\":1}"
             "{\"\\u0061\":1}"
        && not
             (JsonValues.json_equivalent "{\"a\":1}"
                "{\"a\":2}")
        && JsonValues.json_equivalent "\"a\"" "\"\\u0061\""
      then "json-equality-order-shape"
      else "json-equality-order-mismatch"
  | "json-equality-decimal" ->
      if
        JsonValues.json_equivalent "0.0120" "12e-3"
        && not (JsonValues.json_equivalent "-0" "0")
        && JsonValues.json_equivalent "100" "1e2"
        && not
             (JsonValues.json_equivalent "1e99999999999999999999"
                "1e99999999999999999998")
        && JsonValues.decimal_parts "0.0120"
           = Some (false, "12", -3L)
      then "json-equality-decimal-shape"
      else "json-equality-decimal-mismatch"
  | "json-equality-repeated-keys" ->
      if
        JsonValues.json_equivalent "{\"a\":1,\"a\":2}"
          "{\"a\":1,\"a\":2}"
        && not
             (JsonValues.json_equivalent "{\"a\":1,\"b\":2}"
                "{\"b\":2,\"a\":1,\"a\":9}")
        && JsonValues.json_equivalent "{\"a\":1,\"b\":2}"
             "{\"b\":2,\"a\":1}"
      then "json-equality-repeated-shape"
      else "json-equality-repeated-mismatch"
  | "redacted-strings" ->
      let r = JsonValues.redacted_of_string "secret-value" in
      let s = JsonValues.serde_redacted_of_redacted r in
      if
        JsonValues.redacted_debug r = "<redacted>"
        && JsonValues.redacted_serialize r = "secret-value"
        && JsonValues.serde_redacted_serialize s = "[redacted]"
        && JsonValues.redacted_into_inner
             (JsonValues.redacted_deserialize "x")
           = "x"
      then "redacted-shape"
      else "redacted-mismatch"
  | "cached-string-sharing" ->
      let a =
        JsonValues.cached_str_of_string
          "local message override"
      in
      let b =
        JsonValues.cached_str_deserialize
          "local message override"
      in
      if
        JsonValues.cached_str_as_str a
        == JsonValues.cached_str_as_str b
        && JsonValues.cached_str_is_inline
             (JsonValues.cached_str_of_string "é")
        && JsonValues.cached_str_serialize a
           = "local message override"
        && JsonValues.cached_str_ts_name = "string"
      then "cached-str-shape"
      else "cached-str-mismatch"
  | "approval-presets" ->
      let presets = ApprovalPresets.builtin_approval_presets in
      if
        List.map
          (fun p -> p.ApprovalPresets.preset_id)
          presets
        = [ "read-only"; "auto"; "full-access" ]
        && (match presets with
            | [ _; _; full ] ->
                full.ApprovalPresets.preset_approval
                = ApprovalPresets.Approval_never
                && full.ApprovalPresets.preset_permission_profile
                   = ApprovalPresets.Profile_disabled
            | _ -> false)
        && ApprovalPresets.builtin_permission_profile_for_active
             (ApprovalPresets.active_permission_profile_new
                ":workspace")
           = Some ApprovalPresets.Profile_workspace_write
        && ApprovalPresets.builtin_permission_profile_for_active
             { ApprovalPresets.profile_id = ":workspace";
               ApprovalPresets.extends = Some ":read-only" }
           = None
        && ApprovalPresets.builtin_permission_profile_for_active
             (ApprovalPresets.active_permission_profile_new
                ":unknown")
           = None
      then "approval-presets-shape"
      else "approval-presets-mismatch"
  | "scan-expansion-home-json" ->
      if
        scan_expansion_home_json_count = 25
        && scan_registry_home_json_count = 169
        && scan_registry_home_json_validate () = Ok ()
        && scan_detail_home_json_complete ()
        && List.for_all
             (fun p ->
               scan_id_registered_home_json p.pending_scan_id)
             pending_differentials_home_json
      then "scan-home-json-shape"
      else "scan-home-json-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_home_json () =
  Interp.precomputed_run precomputed_goldens_home_json
    precomputed_actual_home_json

let scan_home_json_values_remaining_long_tail =
  [ "pending goldens home/json/presets close only in the \
     differential loop (crate/platform/PTY capture); pending \
     never passes";
    "filename norm scan is resident (cfg-145): re-run over \
     every occx directory each round, rename residue to \
     semantic class/module names before other work";
    "differential scan execution itself (169 surfaces: \
     cfg-01..cfg-169 in COVERAGE.md)" ]
