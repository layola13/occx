(* Crate goldens / deciding cases, round 19.
   Registration only; no capture executed (hard rule).
   ococ reuse (header-named, no dune dep): mini/
   mini_live, tui_notty, tui_input, tui_dialog,
   permission.ml, tui_util.  0 lines moved. *)
module L = Codex_blossom_geometry
module C = Codex_clipboard_copy_grid
module P = Codex_precision_hyperlink_daybreak
module S = Codex_diff_scan_blossom_clipboard

type capture_route =
  | Crate_data | Oracle_pty | Upstream_snapshot
  | Platform_oracle | Host_library

type classifier = Pin | Convention | Resolution | Inconclusive

type deciding_case = {
  name : string;
  route : capture_route;
  probe : string;
  pinned : string;
  alternative : string;
  classifier : classifier;
}

let case name route probe pinned alternative classifier =
  { name; route; probe; pinned; alternative; classifier }

let deciding_cases =
  [ case "blossom paths verbatim" Crate_data
      "paths.rs CODEX/OPENAI strings + bounds"
      "1030/3912 chars embedded in blossom_geometry, bounds pinned"
      "bounds-only approximation" Pin;
    case "blossom coverage sampling" Upstream_snapshot
      "fractional x/y ranges, small terminal"
      "8 sub-rows, winding fill, overlap/8 f32 mask"
      "point sampling per pixel" Pin;
    case "blossom field chamfer" Crate_data
      "boundary seed, forward/reverse passes"
      "0.5 seed, weights 1/1/sqrt2/sqrt2, sign by inside"
      "exact Euclidean distance" Pin;
    case "blossom lighting light bg" Oracle_pty
      "light fg/bg vs dark palette"
      "shadow 0.65bg+0.35key, fill/rim/highlight = key"
      "fixed palette always" Pin;
    case "block depth cap" Upstream_snapshot
      "nesting depth 64 vs 65 close order"
      "counted past cap, not linked; pop only within cap"
      "truncate ancestry at cap" Pin;
    case "table cell_at padding" Upstream_snapshot
      "offset in padding, grid vs record layout"
      "fragment, then grid partition, then adjacent space"
      "nearest fragment always" Pin;
    case "table standalone literal" Upstream_snapshot
      "entire selection single literal cell"
      "PlainText literal, no pipe table"
      "Markdown single-cell table" Pin;
    case "table rectangle escape" Upstream_snapshot
      "rectangle plain with pipe/backslash in cells"
      "backslash first, then pipe escaped"
      "pipe only" Pin;
    case "worker busy retain primary" Platform_oracle
      "automatic selection while copy pending"
      "PRIMARY retained with owner, CLIPBOARD dropped"
      "queue both" Pin;
    case "worker setup deadline" Platform_oracle
      "delivery begins at 5s boundary"
      "begin before deadline must finish; after, abandoned"
      "cancel mid-delivery" Pin;
    case "wsl clip input parity" Platform_oracle
      "even/odd single-line ASCII, tab, newline"
      "even gets trailing NUL, non-graphic rejected"
      "always PowerShell" Pin;
    case "primary never forwarded" Platform_oracle
      "ssh/tmux/WSL session selection"
      "local Linux only, unavailable wording elsewhere"
      "OSC52 primary fallback" Pin;
    case "hyperlink paragraph trim" Oracle_pty
      "leading spaces + wrapped link + scroll"
      "Wrap trim=false, scroll shared text/links"
      "trimmed wrap" Pin;
    case "hyperlink source prefix" Upstream_snapshot
      "gutter + wrapped fragment before source start"
      "prefix_bytes grows by pre-source part, capped"
      "recompute from visible text" Pin;
    case "daybreak missing discovery" Upstream_snapshot
      "no programs, empty cyber list, ineligible+enabled"
      "None automatic; ineligible+enabled errors"
      "treat missing as no access" Pin;
    case "daybreak notice exclusions" Upstream_snapshot
      "auto/blue-latest/red-latest/reserve/codex-auto-*"
      "excluded from switch target, blue default first"
      "picker order only" Pin;
    case "inline vis fence gate" Upstream_snapshot
      "directive inside unclosed fence"
      "code lines untouched to EOF"
      "rewrite everywhere" Pin;
    case "inline vis malformed drop" Upstream_snapshot
      "marker line without closer vs with closer"
      "closer -> unavailable; no closer -> dropped empty"
      "unavailable always" Pin;
    case "viewer csp shell" Upstream_snapshot
      "frame-src none in frame, self in shell"
      "sandbox allow-scripts only, srcdoc escaped"
      "allow-same-origin" Pin;
    case "viewer symlink gate" Platform_oracle
      "canonical viewer dir differs, fragment over 2MiB"
      "materialize errors verbatim, no write"
      "follow symlinks" Pin;
  ]

let deciding_case_count = List.length deciding_cases

let recomputed_pins =
  [ ("live19 geometry", L.geometry_pins_hold);
    ("clipboard19", C.clipboard19_pins_hold);
    ("precision_hyperlink_daybreak", P.precision_hyperlink_daybreak_pins_hold);
    ("scan19 valid", S.scan_registry_valid);
    ("scan19 new 24", S.new_entry_count = 24);
    ("scan19 cumulative 96", S.cumulative_entry_count = 96);
    ( "paths lengths",
      String.length L.codex_path = 1030
      && String.length L.openai_path = 3912 ) ]

let recomputed_pins_all_hold =
  List.for_all snd recomputed_pins

let upstream_test_counts =
  [ ("empty_state_animation_tests", 8);
    ("markdown_copy table_tests", 1);
    ("clipboard_copy worker_tests", 12);
    ("clipboard_copy wsl_tests", 2);
    ("daybreak_tests", 4);
    ("inline_visualization_tests", 20) ]
